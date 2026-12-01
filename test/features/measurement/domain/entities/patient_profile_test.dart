import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

void main() {
  final measurementDate = DateTime(2026, 3, 1);

  group('PatientProfile.fromBirthDate', () {
    test('derives the exact age from the birth date', () {
      final profile = PatientProfile.fromBirthDate(
        sex: Sex.female,
        birthDate: DateTime(2025, 6, 1),
        measurementDate: measurementDate,
      );

      expect(profile.sex, Sex.female);
      expect(
        profile.months,
        Age.fromDates(
          birthDate: DateTime(2025, 6, 1),
          measurementDate: measurementDate,
        ).months,
      );
      expect(profile.months, closeTo(9, 0.05));
    });

    test('keeps the fraction of a month a typed age would round away', () {
      final profile = PatientProfile.fromBirthDate(
        sex: Sex.male,
        birthDate: measurementDate.subtract(const Duration(days: 10)),
        measurementDate: measurementDate,
      );

      expect(profile.months, closeTo(0.33, 0.01));
    });

    test('keeps the dates it was read at, not only the age between them', () {
      final profile = PatientProfile.fromBirthDate(
        sex: Sex.female,
        birthDate: DateTime(2025, 6, 1),
        measurementDate: measurementDate,
      );

      expect(profile.birthDate, DateTime(2025, 6, 1));
      expect(profile.measurementDate, measurementDate);
      expect(
        profile.age,
        Age.fromDates(
          birthDate: DateTime(2025, 6, 1),
          measurementDate: measurementDate,
        ),
        reason:
            'the age is derived from the dates and cannot disagree with '
            'them, which is what lets the header print a calendar age',
      );
    });

    test('rejects a birth date after the measurement date', () {
      expect(
        () => PatientProfile.fromBirthDate(
          sex: Sex.male,
          birthDate: DateTime(2026, 3, 2),
          measurementDate: measurementDate,
        ),
        throwsArgumentError,
      );
    });

    test('rejects an age the bundled standards do not cover', () {
      expect(
        () => PatientProfile.fromBirthDate(
          sex: Sex.male,
          birthDate: measurementDate.subtract(
            const Duration(days: PatientProfile.maxDays + 1),
          ),
          measurementDate: measurementDate,
        ),
        throwsArgumentError,
        reason: 'the coverage stops at ${PatientProfile.maxDays} days',
      );
    });

    test('accepts exact 5th birthday across two leap years and day 1856', () {
      final fifthBirthday = PatientProfile.fromBirthDate(
        sex: Sex.male,
        birthDate: DateTime(2021, 3, 1),
        measurementDate: measurementDate,
      );
      final maxCovered = PatientProfile.fromBirthDate(
        sex: Sex.female,
        birthDate: measurementDate.subtract(
          const Duration(days: PatientProfile.maxDays),
        ),
        measurementDate: measurementDate,
      );

      expect(fifthBirthday.months, closeTo(PatientProfile.maxMonths, 0.05));
      expect(maxCovered.age.days, PatientProfile.maxDays);
    });
  });

  group('PatientProfile', () {
    test(
      'can build an uncovered age on purpose, for the WHO layer to report',
      () {
        final profile = PatientProfile(
          sex: Sex.male,
          birthDate: DateTime(2019, 1, 1),
          measurementDate: DateTime(2025, 1, 1),
        );

        expect(
          profile.months,
          greaterThan(PatientProfile.maxMonths),
          reason:
              'the calculation is the layer that has to report an age the '
              'data does not cover, not the profile',
        );
      },
    );
  });
}
