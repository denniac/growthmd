import 'package:growthmd/features/measurement/domain/entities/growth_result.dart';
import 'package:growthmd/features/measurement/domain/entities/patient_profile.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// Everything the results header prints, already formatted for a reader.
///
/// The header is the one place that says who the percentiles belong to, so the
/// mapper is what turns a result into those words: the age in the calendar units
/// a professional reads an age in, the sex the standards were read for, and the
/// WHO coverage they were read from. `ResultsPatientHeader` stays a printer and
/// never derives a value of its own, so it cannot print an age the calculation
/// did not use.
final class ResultsPatientHeaderPresentation {
  const ResultsPatientHeaderPresentation({
    required this.patientName,
    required this.sexLabel,
    required this.ageLabel,
    required this.referenceLabel,
  });

  /// The header of a round that has already been calculated.
  ///
  /// The age comes from the profile the percentiles were scored with, not from a
  /// fresh reading of the clock, so the header states the age the result belongs
  /// to even when the page is left open past midnight.
  factory ResultsPatientHeaderPresentation.fromResult({
    required GrowthResult result,
    required String patientName,
  }) {
    final profile = result.profile;

    return ResultsPatientHeaderPresentation(
      patientName: patientName,
      sexLabel: profile.sex.label,
      ageLabel: exactAgeLabel(
        birthDate: profile.birthDate,
        measurementDate: profile.measurementDate,
      ),
      referenceLabel: whoCoverageLabel(),
    );
  }

  /// The name the round was measured for.
  final String patientName;

  /// `Masculino`, `Femenino`: the sex the standards were read for.
  final String sexLabel;

  /// `9 meses 12 días`, `2 años 3 meses y 4 días`.
  final String ageLabel;

  /// The age range the bundled WHO tables cover, `0–60 meses`.
  final String referenceLabel;
}

/// The sex the standards were read for, as the header reports it.
extension SexPresentation on Sex {
  String get label => switch (this) {
    Sex.female => 'Femenino',
    Sex.male => 'Masculino',
  };
}

/// The age range the WHO standards bundled with the app cover, which is the
/// range a percentile on this device can come from.
///
/// It is read off [PatientProfile.maxMonths] rather than written out, so the
/// badge cannot claim a coverage the data does not have. The en dash is closed
/// up (`0–60`, no spaces) to read exactly like the badge MEDIR and HISTORIAL
/// carry.
String whoCoverageLabel() => '0–${PatientProfile.maxMonths.toInt()} meses';

/// The age of the child at the moment the standards were read, in the units a
/// professional states an age in: `9 meses 12 días`, `1 mes`, `2 años 3 meses
/// y 4 días`.
///
/// A child up to two years old is read in months, because that is the unit the
/// WHO tables are published in and a month is what the reference moves by; past
/// two years the same age is read in years, months and days, because that is
/// how a paediatrician states it. A component that came out at zero is left out
/// rather than printed as `0 meses`.
String exactAgeLabel({
  required DateTime birthDate,
  required DateTime measurementDate,
}) {
  final age = _calendarAge(
    birthDate: birthDate,
    measurementDate: measurementDate,
  );

  final months = age.years * 12 + age.months;

  if (months > 24) {
    final parts = <String>[
      if (age.years > 0) _units(age.years, 'año', 'años'),
      if (age.months > 0) _units(age.months, 'mes', 'meses'),
    ];

    if (age.days > 0) {
      parts.add(
        '${parts.isEmpty ? '' : 'y '}${_units(age.days, 'día', 'días')}',
      );
    }

    return parts.join(' ');
  }

  final parts = <String>[if (months > 0) _units(months, 'mes', 'meses')];

  if (age.days > 0) parts.add(_units(age.days, 'día', 'días'));

  return parts.isEmpty ? _units(months, 'mes', 'meses') : parts.join(' ');
}

/// The whole years, months and days between two dates.
({int years, int months, int days}) _calendarAge({
  required DateTime birthDate,
  required DateTime measurementDate,
}) {
  var years = measurementDate.year - birthDate.year;
  var months = measurementDate.month - birthDate.month;

  if (months < 0) {
    years -= 1;
    months += 12;
  }

  var anniversary = _addMonths(birthDate, years * 12 + months);

  // A birth date on the 29th to the 31st has no counterpart in a shorter month,
  // so the anniversary is clamped to the last day of that month and the last
  // whole month is the one before it.
  if (anniversary.isAfter(measurementDate)) {
    months -= 1;

    if (months < 0) {
      years -= 1;
      months += 12;
    }

    anniversary = _addMonths(birthDate, years * 12 + months);
  }

  return (
    years: years,
    months: months,
    days: measurementDate.difference(anniversary).inDays,
  );
}

/// [date] moved [months] calendar months on, clamped to the last day of the
/// month it lands in.
///
/// The result keeps [date]'s zone: a UTC birth date rebuilt in local time would
/// compare against the measurement date from the other side of a timezone
/// offset, and the age would come out a day short.
DateTime _addMonths(DateTime date, int months) {
  final target = date.month + months;
  final year = date.year + (target - 1) ~/ 12;
  final month = (target - 1) % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  final day = date.day > lastDay ? lastDay : date.day;

  return date.isUtc
      ? DateTime.utc(year, month, day)
      : DateTime(year, month, day);
}

/// `1 mes`, `2 meses`: Spanish counts one in the singular, and `mes` does not
/// pluralise by adding an `s`.
String _units(int value, String singular, String plural) =>
    '$value ${value == 1 ? singular : plural}';
