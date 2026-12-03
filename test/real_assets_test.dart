import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_chart_data.dart'
    as chart;
import 'package:growthmd/features/measurement/adapter/datasources/who_standard_json_data_source.dart';
import 'package:growthmd/features/measurement/adapter/repositories/who_standard_repository_impl.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/features/measurement/presentation/models/growth_chart_data_builder.dart';

/// These tests deliberately use the real adapters and the real `rootBundle`
/// instead of fakes.
///
/// The rest of the suite stubs the asset layer, which means it would keep
/// passing even if `pubspec.yaml` dropped an asset or a path were renamed: the
/// failure would only show up as a silent empty state in the running app. This
/// is the guard against that.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the bundled WHO standards asset', () {
    late WhoStandardRepository repository;

    setUp(() {
      repository = WhoStandardRepositoryImpl(WhoStandardJsonDataSource());
    });

    test('is declared and readable through the real asset bundle', () async {
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.female,
        position: 365,
      );

      expect(rows, isNotEmpty);
    });

    test(
      'resolves every indicator for both sexes from the real bundle',
      () async {
        for (final indicator in GrowthIndicator.values) {
          for (final sex in Sex.values) {
            final rows = await repository.getStandards(
              indicator: indicator,
              sex: sex,
              position: _representativePosition(indicator),
            );

            expect(
              rows,
              isNotEmpty,
              reason: '$indicator/$sex resolved nothing from the real asset',
            );
          }
        }
      },
    );

    test('weight-for-length resolves far outside its grouping key', () async {
      // 100 cm lives under the "0-24" grouping, which is spreadsheet
      // provenance, not a coverage boundary.
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.weightForLength,
        sex: Sex.male,
        position: 100,
      );

      expect(rows, isNotEmpty);
    });

    test('weight-for-height resolves far outside its grouping key', () async {
      // 110 cm lives under the "24-60" grouping.
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.weightForHeight,
        sex: Sex.male,
        position: 110,
      );

      expect(rows, isNotEmpty);
    });

    test('arm circumference resolves from day 91 onward', () async {
      // 180 days lives under the "3-60" grouping.
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.armCircumferenceForAge,
        sex: Sex.male,
        position: 180,
      );

      expect(rows, isNotEmpty);
    });

    test('length-for-age resolves through the combined WHO key', () async {
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.lengthForAge,
        sex: Sex.male,
        position: 365,
      );

      expect(rows, isNotEmpty);
    });
  });

  group('the WHO calculation over the real asset', () {
    test('scores a whole measurement round end to end', () async {
      final calculator = GrowthCalculator(
        WhoStandardRepositoryImpl(WhoStandardJsonDataSource()),
      );

      final result = await calculator.calculate(
        measurements: const Measurements(
          weight: 7.5,
          height: 67,
          headCircumference: 43,
        ),
        profile: PatientProfile(
          sex: Sex.female,
          birthDate: DateTime(2024, 1, 15),
          measurementDate: DateTime(2024, 10, 15),
        ),
      );

      expect(result.points, hasLength(4));

      for (final point in result.points) {
        expect(
          point.percentile,
          inInclusiveRange(0, 100),
          reason: '${point.indicator} produced a percentile off the scale',
        );
        expect(
          point.zScore.abs(),
          lessThan(10),
          reason: '${point.indicator} produced an implausible z-score',
        );
        expect(
          point.referencePosition,
          closeTo(9, 1),
          reason: '${point.indicator} was scored at the wrong age',
        );
      }
    });

    test(
      'an age past the published coverage fails instead of scoring',
      () async {
        final calculator = GrowthCalculator(
          WhoStandardRepositoryImpl(WhoStandardJsonDataSource()),
        );

        await expectLater(
          calculator.calculate(
            measurements: const Measurements(weight: 20, height: 110),
            profile: PatientProfile(
              sex: Sex.male,
              birthDate: DateTime(2019, 1, 15),
              measurementDate: DateTime(2025, 1, 15),
            ),
          ),
          throwsA(isA<WhoStandardOutOfRangeException>()),
        );
      },
    );

    test('scores all 8 simultaneous indicators for <24m (weightForLength) and '
        '>=24m (weightForHeight)', () async {
      final calculator = GrowthCalculator(
        WhoStandardRepositoryImpl(WhoStandardJsonDataSource()),
      );

      final underTwo = await calculator.calculate(
        measurements: const Measurements(
          weight: 9.6,
          height: 75.7,
          headCircumference: 46.0,
          armCircumference: 14.6,
          tricepsSkinfold: 8.1,
          subscapularSkinfold: 6.5,
          lengthPosition: LengthMeasurementPosition.recumbent,
        ),
        profile: PatientProfile.fromBirthDate(
          sex: Sex.male,
          birthDate: DateTime.utc(2024, 1, 1),
          measurementDate: DateTime.utc(2024, 12, 31), // 365 days
        ),
      );

      expect(underTwo.points.map((p) => p.indicator), [
        GrowthIndicator.weightForAge,
        GrowthIndicator.lengthForAge,
        GrowthIndicator.weightForLength,
        GrowthIndicator.bmiForAge,
        GrowthIndicator.headCircumferenceForAge,
        GrowthIndicator.armCircumferenceForAge,
        GrowthIndicator.tricepsSkinfoldForAge,
        GrowthIndicator.subscapularSkinfoldForAge,
      ]);

      final overTwo = await calculator.calculate(
        measurements: const Measurements(
          weight: 14.2,
          height: 96.0,
          headCircumference: 49.5,
          armCircumference: 15.8,
          tricepsSkinfold: 8.0,
          subscapularSkinfold: 6.0,
          lengthPosition: LengthMeasurementPosition.standing,
        ),
        profile: PatientProfile.fromBirthDate(
          sex: Sex.female,
          birthDate: DateTime.utc(2022, 1, 1),
          measurementDate: DateTime.utc(2025, 1, 1), // 1096 days
        ),
      );

      expect(overTwo.points.map((p) => p.indicator), [
        GrowthIndicator.weightForAge,
        GrowthIndicator.lengthForAge,
        GrowthIndicator.weightForHeight,
        GrowthIndicator.bmiForAge,
        GrowthIndicator.headCircumferenceForAge,
        GrowthIndicator.armCircumferenceForAge,
        GrowthIndicator.tricepsSkinfoldForAge,
        GrowthIndicator.subscapularSkinfoldForAge,
      ]);
    });

    test(
      'arm circumference before day 91 raises WhoStandardOutOfRangeException',
      () async {
        final calculator = GrowthCalculator(
          WhoStandardRepositoryImpl(WhoStandardJsonDataSource()),
        );

        await expectLater(
          calculator.calculate(
            measurements: const Measurements(
              weight: 4.5,
              height: 54.0,
              armCircumference: 11.0,
            ),
            profile: PatientProfile.fromBirthDate(
              sex: Sex.male,
              birthDate: DateTime.utc(2025, 1, 1),
              measurementDate: DateTime.utc(2025, 1, 31), // 30 days (< 91)
            ),
          ),
          throwsA(isA<WhoStandardOutOfRangeException>()),
        );
      },
    );
  });

  group('the WHO reference curves over the real asset', () {
    late GrowthCurveCalculator calculator;

    setUp(() {
      calculator = GrowthCurveCalculator(
        WhoStandardRepositoryImpl(WhoStandardJsonDataSource()),
      );
    });

    test('reads a curve for every charted indicator and both sexes', () async {
      for (final indicator in [
        GrowthIndicator.weightForAge,
        GrowthIndicator.lengthForAge,
        GrowthIndicator.headCircumferenceForAge,
      ]) {
        for (final sex in Sex.values) {
          final curve = await calculator.calculate(
            indicator: indicator,
            sex: sex,
            fromMonth: 0,
            toMonth: 24,
          );

          expect(
            curve.rows,
            hasLength(25),
            reason: '$indicator/$sex charted ${curve.rows.length} months',
          );
        }
      }
    });

    test(
      'matches the published weight-for-age bands of a boy at 12 months',
      () async {
        final curve = await calculator.calculate(
          indicator: GrowthIndicator.weightForAge,
          sex: Sex.male,
          fromMonth: 12,
          toMonth: 12,
        );

        final row = curve.rows.single;

        // WHO Child Growth Standards, boys 0-5 years, weight-for-age at 12 months.
        expect(row.p3, closeTo(7.7, 0.15));
        expect(row.p15, closeTo(8.6, 0.15));
        expect(row.p50, closeTo(9.6, 0.05));
        expect(row.p85, closeTo(10.8, 0.15));
        expect(row.p97, closeTo(11.8, 0.15));
      },
    );

    test('never crosses its own bands and always rises with age', () async {
      final curve = await calculator.calculate(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.male,
        fromMonth: 0,
        toMonth: 24,
      );

      for (final row in curve.rows) {
        expect(row.p3, lessThan(row.p15));
        expect(row.p15, lessThan(row.p50));
        expect(row.p50, lessThan(row.p85));
        expect(row.p85, lessThan(row.p97));
      }

      for (var month = 1; month < curve.rows.length; month++) {
        expect(
          curve.rows[month].p50,
          greaterThan(curve.rows[month - 1].p50),
          reason: 'the median weight of a boy cannot fall at month $month',
        );
      }
    });

    test('reads the same median the round is scored against', () async {
      // Nine months is what the round below is scored at.
      final result =
          await GrowthCalculator(
            WhoStandardRepositoryImpl(WhoStandardJsonDataSource()),
          ).calculate(
            measurements: const Measurements(weight: 7.5, height: 67),
            profile: PatientProfile(
              sex: Sex.female,
              birthDate: DateTime(2024, 1, 15),
              measurementDate: DateTime(2024, 10, 15),
            ),
          );

      final curve = await calculator.calculate(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.female,
        fromMonth: 0,
        toMonth: 24,
      );

      final weight = result.points.firstWhere(
        (point) => point.indicator == GrowthIndicator.weightForAge,
      );

      expect(
        curve.rows[9].p50,
        closeTo(weight.m, 1e-9),
        reason:
            'the charted P50 is the median the percentile was scored '
            'against',
      );
    });

    test('stops at the end of the coverage instead of failing', () async {
      // The bundled tables cover 0-60 months; asking for more is a shorter
      // chart, not a typed failure.
      final curve = await calculator.calculate(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.female,
        fromMonth: 55,
        toMonth: 72,
      );

      expect(curve.lastMonth, 60);
    });

    test('never charts a band outside the value axis', () async {
      const indicators = {
        GrowthIndicator.weightForAge: chart.GrowthChartIndicator.weight,
        GrowthIndicator.lengthForAge: chart.GrowthChartIndicator.height,
        GrowthIndicator.headCircumferenceForAge:
            chart.GrowthChartIndicator.headCircumference,
      };

      for (final entry in indicators.entries) {
        for (final sex in Sex.values) {
          final curve = await calculator.calculate(
            indicator: entry.key,
            sex: sex,
            fromMonth: 0,
            toMonth: 60,
          );

          final data = GrowthChartDataBuilder.fromCurve(
            indicator: entry.value,
            rows: curve.rows,
          );

          expect(data.maxMonths, 60);

          for (final band in [
            data.p3,
            data.p15,
            data.p50,
            data.p85,
            data.p97,
          ]) {
            for (final point in band) {
              expect(
                point.value,
                inInclusiveRange(data.minValue, data.maxValue),
                reason:
                    '${entry.key}/$sex charts ${point.value} outside '
                    '${data.minValue}-${data.maxValue}',
              );
            }
          }
        }
      }
    });

    test('scales the height axis to the band instead of cutting it', () async {
      // The height band reaches 118.7 cm by 60 months. A fixed 110 cm ceiling
      // drew the top of the reference off the chart while still painting it as
      // if the standard ended there.
      final curve = await calculator.calculate(
        indicator: GrowthIndicator.lengthForAge,
        sex: Sex.male,
        fromMonth: 0,
        toMonth: 60,
      );

      final data = GrowthChartDataBuilder.fromCurve(
        indicator: chart.GrowthChartIndicator.height,
        rows: curve.rows,
      );

      expect(data.maxValue, greaterThanOrEqualTo(118.7));
      expect(data.maxValue % 10, 0, reason: 'the labels stay round numbers');
    });
  });
}

double _representativePosition(GrowthIndicator indicator) =>
    switch (indicator) {
      GrowthIndicator.weightForLength => 50,
      GrowthIndicator.weightForHeight => 90,
      _ => 365,
    };
