import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/measurement/domain/entities/age.dart';

void main() {
  group('Age.fromDays', () {
    test('exposes the exact day count', () {
      expect(Age.fromDays(400).days, 400);
    });

    test('converts days to years using 365.25 day years', () {
      expect(Age.fromDays(365).years, closeTo(365 / 365.25, 1e-12));
    });

    test('converts days to months using 30.4375 day months', () {
      expect(Age.fromDays(365).months, closeTo(365 / 30.4375, 1e-12));
    });

    test('accepts zero days', () {
      expect(Age.fromDays(0).days, 0);
    });

    test('rejects a negative day count', () {
      expect(() => Age.fromDays(-1), throwsArgumentError);
    });
  });

  group('Age.fromDates', () {
    test('counts whole days between two dates', () {
      final age = Age.fromDates(
        birthDate: DateTime(2024, 1, 1),
        measurementDate: DateTime(2025, 1, 1),
      );

      expect(age.days, 366);
    });

    test('returns zero days on the birth date', () {
      final birthDate = DateTime(2024, 6, 15);

      final age = Age.fromDates(
        birthDate: birthDate,
        measurementDate: birthDate,
      );

      expect(age.days, 0);
    });

    test('rejects a measurement date before the birth date', () {
      expect(
        () => Age.fromDates(
          birthDate: DateTime(2025, 1, 1),
          measurementDate: DateTime(2024, 1, 1),
        ),
        throwsArgumentError,
      );
    });

    test('handles a leap day birthday', () {
      final age = Age.fromDates(
        birthDate: DateTime(2024, 2, 29),
        measurementDate: DateTime(2025, 2, 28),
      );

      expect(age.days, 365);
    });
  });

  group('equality', () {
    test('two ages with the same day count are equal', () {
      expect(Age.fromDays(120), Age.fromDays(120));
      expect(Age.fromDays(120).hashCode, Age.fromDays(120).hashCode);
    });

    test('ages with a different day count are not equal', () {
      expect(Age.fromDays(120), isNot(Age.fromDays(121)));
    });

    test('an age equals itself', () {
      const days = 90;
      final age = Age.fromDays(days);

      expect(age, same(age));
    });
  });
}
