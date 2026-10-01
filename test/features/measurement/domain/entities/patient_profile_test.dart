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
          birthDate: DateTime(2020, 3, 2),
          measurementDate: measurementDate,
        ),
        throwsArgumentError,
        reason: 'the coverage stops at ${PatientProfile.maxMonths} months',
      );
    });

    test('accepts the oldest covered age', () {
      final profile = PatientProfile.fromBirthDate(
        sex: Sex.male,
        birthDate: DateTime(2021, 3, 1),
        measurementDate: measurementDate,
      );

      expect(profile.months, closeTo(PatientProfile.maxMonths, 0.05));
    });
  });
}
