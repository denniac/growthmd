import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/adapter/datasources/who_standard_json_data_source.dart';
import 'package:growthmd/features/measurement/adapter/repositories/who_standard_repository_impl.dart';
import 'package:growthmd/features/measurement/application/exceptions.dart';
import 'package:growthmd/features/measurement/domain/calculators/growth_calculator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/measurements.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/domain/repositories/who_standard_repository.dart';
import 'package:growthmd/features/patient/adapter/patient_local_device_repository.dart';
import 'package:growthmd/features/patient/application/patient_repository.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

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

    setUp(() => repository = PatientLocalDeviceRepository());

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
}

double _representativePosition(GrowthIndicator indicator) =>
    switch (indicator) {
      GrowthIndicator.weightForLength => 50,
      GrowthIndicator.weightForHeight => 90,
      _ => 12,
    };
