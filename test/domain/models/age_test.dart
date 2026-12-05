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

    test('ignores time-of-day and UTC vs local mismatches', () {
      final utcToLocal = Age.fromDates(
        birthDate: DateTime.utc(2024, 1, 1),
        measurementDate: DateTime(2024, 1, 16, 23, 30),
      );
      final lateToEarly = Age.fromDates(
        birthDate: DateTime(2024, 1, 1, 23, 0),
        measurementDate: DateTime(2024, 1, 2, 1, 0),
      );

      expect(utcToLocal.days, 15);
      expect(lateToEarly.days, 1);
    });
  });

  group('Age.fromMonths', () {
    test('converts months into WHO days', () {
      expect(Age.fromMonths(9).days, (9 * 30.4375).round());
    });

    test('keeps a fractional month', () {
      // A two-week-old is half a month, and rounding it to zero would score it
      // as a newborn.
      expect(Age.fromMonths(0.5).days, 15);
      expect(Age.fromMonths(0.5).months, closeTo(0.5, 0.05));
    });

    test('accepts zero months', () {
      expect(Age.fromMonths(0).days, 0);
    });

    test('rejects a negative number of months', () {
      expect(() => Age.fromMonths(-0.5), throwsArgumentError);
    });

    test('round-trips through months within the half day it rounds to', () {
      // WHO standards are published per month but the age is stored in whole
      // days, so the conversion loses at most half a day - 0.016 months.
      expect(Age.fromMonths(14).months, closeTo(14, 0.02));
      expect(Age.fromMonths(47).months, closeTo(47, 0.02));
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
