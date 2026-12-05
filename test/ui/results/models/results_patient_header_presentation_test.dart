import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_indicator.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_point.dart';
import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/measurement/presentation/models/results_patient_header_presentation.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// The age between two dates as the header reads it.
String _age(DateTime birthDate, DateTime measurementDate) =>
    exactAgeLabel(birthDate: birthDate, measurementDate: measurementDate);

void main() {
  group('fromResult', () {
    final header = ResultsPatientHeaderPresentation.fromResult(
      result: GrowthResult(
        profile: PatientProfile(
          sex: Sex.female,
          birthDate: DateTime(2024, 1, 15),
          measurementDate: DateTime(2024, 10, 28),
        ),
        points: [
          GrowthPoint(
            indicator: GrowthIndicator.weightForAge,
            sex: Sex.female,
            value: 7.5,
            referencePosition: 9.5,
            l: 0,
            m: 7.5,
            s: 1,
            zScore: 0,
            percentile: 50,
          ),
        ],
      ),
      patientName: 'Emilia Valentina Rodríguez Gómez',
    );

    test('names the patient the round was measured for', () {
      expect(header.patientName, 'Emilia Valentina Rodríguez Gómez');
    });

    test('names the sex the standards were read for', () {
      expect(header.sexLabel, 'Femenino');
      expect(Sex.male.label, 'Masculino');
    });

    test('reads the age the percentiles were actually scored at', () {
      expect(
        header.ageLabel,
        '9 meses 13 días',
        reason:
            'a header that re-derived the age could disagree with the '
            'result it heads',
      );
    });

    test('reports the coverage the bundled WHO tables actually have', () {
      expect(header.referenceLabel, '0–60 meses');
      expect(
        whoCoverageLabel(),
        '0–${PatientProfile.maxMonths.toInt()} meses',
        reason: 'the badge must not claim a coverage the data does not have',
      );
    });
  });

  group('exact age', () {
    test('reads a young child in months and days', () {
      expect(_age(DateTime(2024, 1, 15), DateTime(2024, 2, 5)), '21 días');
      expect(_age(DateTime(2024, 1, 15), DateTime(2024, 10, 15)), '9 meses');
      expect(
        _age(DateTime(2024, 1, 15), DateTime(2024, 11, 17)),
        '10 meses 2 días',
      );
    });

    test('reads a child of two years in months, the unit WHO moves by', () {
      expect(_age(DateTime(2022, 10, 2), DateTime(2024, 10, 2)), '24 meses');
      expect(
        _age(DateTime(2022, 10, 2), DateTime(2024, 10, 5)),
        '24 meses 3 días',
      );
    });

    test('reads an older child in years, months and days', () {
      expect(
        _age(DateTime(2021, 1, 15), DateTime(2024, 4, 20)),
        '3 años 3 meses y 5 días',
      );
      expect(
        _age(DateTime(2022, 1, 10), DateTime(2024, 3, 12)),
        '2 años 2 meses y 2 días',
      );
    });

    test('leaves out a component that came out at zero', () {
      expect(
        _age(DateTime(2021, 1, 15), DateTime(2024, 1, 20)),
        '3 años y 5 días',
        reason: 'a whole year is three years, not three years and no months',
      );
      expect(
        _age(DateTime(2021, 2, 10), DateTime(2024, 3, 10)),
        '3 años 1 mes',
      );
    });

    test('counts one in the singular', () {
      expect(_age(DateTime(2024, 1, 15), DateTime(2024, 2, 15)), '1 mes');
      expect(_age(DateTime(2024, 1, 15), DateTime(2024, 2, 16)), '1 mes 1 día');
      expect(
        _age(DateTime(2021, 1, 10), DateTime(2023, 2, 11)),
        '2 años 1 mes y 1 día',
      );
    });

    test('a child one day old reads a day, not a zero', () {
      expect(_age(DateTime(2024, 1, 15), DateTime(2024, 1, 16)), '1 día');
    });

    test('follows the birthday, not an average length of a month', () {
      final birthDate = DateTime(2024, 1, 15);

      expect(_age(birthDate, DateTime(2024, 10, 15)), '9 meses');
      expect(
        _age(birthDate, DateTime(2024, 10, 14)),
        '8 meses 29 días',
        reason:
            '274 days is nine WHO months, but the reader is told the '
            'calendar age, which is the birthday that fixes the WHO month',
      );
    });

    test('clamps a birthday the target month is too short for', () {
      expect(
        _age(DateTime(2021, 1, 31), DateTime(2021, 3, 1)),
        '1 mes 1 día',
        reason: 'February 2021 has no 31st, so the anniversary is its last day',
      );
      expect(_age(DateTime(2021, 1, 31), DateTime(2021, 3, 31)), '2 meses');
      expect(
        _age(DateTime(2020, 2, 29), DateTime(2021, 2, 28)),
        '12 meses',
        reason: 'the first birthday of a 29 February falls on 28 February',
      );
      expect(
        _age(DateTime(2020, 2, 29), DateTime(2021, 3, 1)),
        '12 meses 1 día',
      );
    });

    test('never counts the day before the child was born', () {
      expect(_age(DateTime(2024, 1, 15), DateTime(2024, 1, 15)), '0 meses');
    });
  });
}
