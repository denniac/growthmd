import 'package:growthmd/features/measurement/domain/entities/age.dart';
import 'package:growthmd/features/patient/domain/patient.dart';

/// The demographics every WHO percentile depends on: the child's sex and exact
/// age.
///
/// A roster patient carries both already - sex on the record, age derived from
/// the birth date - so no profile has to be collected for them. A patient who
/// is not in the roster has neither, and the profile sheet asks for exactly
/// these two values: without them no standard can be selected, and picking one
/// blind would produce a wrong percentile.
final class PatientProfile {
  const PatientProfile({required this.sex, required this.age});

  /// Oldest age the bundled standards cover, in months.
  static const double maxMonths = 60;

  /// Builds the profile of a child whose birth date is known.
  ///
  /// The age is derived, never entered: a hand-typed age such as "8 months"
  /// hides up to a month of uncertainty, and the WHO tables move by month, so a
  /// rounded input would silently score the child against the wrong reference.
  ///
  /// Throws [ArgumentError] when [birthDate] is after [measurementDate], or
  /// when the resulting age falls outside the published coverage.
  factory PatientProfile.fromBirthDate({
    required Sex sex,
    required DateTime birthDate,
    required DateTime measurementDate,
  }) {
    final age = Age.fromDates(
      birthDate: birthDate,
      measurementDate: measurementDate,
    );

    if (age.months > maxMonths) {
      throw ArgumentError.value(
        birthDate,
        'birthDate',
        'Age of ${age.months.toStringAsFixed(1)} months is outside the WHO '
            'coverage of $maxMonths months.',
      );
    }

    return PatientProfile(sex: sex, age: age);
  }

  final Sex sex;
  final Age age;

  /// Age on the axis the WHO standards are published for.
  double get months => age.months;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PatientProfile && other.sex == sex && other.age == age;

  @override
  int get hashCode => Object.hash(sex, age);

  @override
  String toString() => 'PatientProfile(sex: $sex, age: $age)';
}
