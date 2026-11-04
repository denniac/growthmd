import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/domain/growth/growth_chart_data.dart' as chart;
import 'package:growthmd/features/measurement/adapter/datasources/who_standard_json_data_source.dart';
import 'package:growthmd/features/measurement/adapter/repositories/who_standard_repository_impl.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_curve_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/adapter/patient_local_device_repository.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';
import 'package:growthmd/presentation/widgets/growth_chart/growth_chart_data_builder.dart';

import 'support/fake_local_store.dart';

/// These tests deliberately use the real adapters and the real `rootBundle`
/// instead of fakes.
///
/// The rest of the suite stubs the asset layer, which means it would keep
/// passing even if `pubspec.yaml` dropped an asset or a path were renamed: the
/// failure would only show up as a silent empty state in the running app. This
/// is the guard against that.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the bundled patients asset', () {
    late PatientRepository repository;

    setUp(
      () => repository = PatientLocalDeviceRepository(store: FakeLocalStore()),
    );

    test('is declared, readable and parses', () async {
      final patients = await repository.getPatients();

      expect(patients, isNotEmpty);
    });

    test('every entry has the fields the UI needs', () async {
      final patients = await repository.getPatients();

      for (final patient in patients) {
        expect(patient.id, isNot(0));
        expect(patient.fullName, isNotEmpty);
        expect(patient.birthDate.year, greaterThan(1900));
        expect(patient.sex, isIn(Sex.values));
      }
    });

    test('resolves a single patient by id', () async {
      final patients = await repository.getPatients();

      final found = await repository.getPatient(patients.first.id);

      expect(found.id, patients.first.id);
    });

    test('a missing id raises a typed failure, not an empty patient', () async {
      await expectLater(repository.getPatient(1), throwsA(isA<Exception>()));
    });
  });

  group('the bundled WHO standards asset', () {
    late WhoStandardRepository repository;

    setUp(() {
      repository = WhoStandardRepositoryImpl(WhoStandardJsonDataSource());
    });

    test('is declared and readable through the real asset bundle', () async {
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.weightForAge,
        sex: Sex.female,
        position: 12,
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

    test('arm circumference resolves below its grouping key', () async {
      // 12 months lives under the "36-60" grouping.
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.armCircumferenceForAge,
        sex: Sex.male,
        position: 12,
      );

      expect(rows, isNotEmpty);
    });

    test('length-for-age resolves through the combined WHO key', () async {
      final rows = await repository.getStandards(
        indicator: GrowthIndicator.lengthForAge,
        sex: Sex.male,
        position: 12,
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
      _ => 12,
    };
