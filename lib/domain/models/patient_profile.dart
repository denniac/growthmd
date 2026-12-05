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
///
/// The two dates are kept and not just the age between them, because an age a
/// professional reads is a calendar age - `2 años 3 meses y 12 días` - and
/// which WHO month that lands on is decided by the child's own birthday, not by
/// an average length of a month. [age] is therefore derived from the dates, so
/// the two can never disagree.
final class PatientProfile {
  /// Builds the profile of an already measured child, without checking that the
  /// WHO tables cover that age.
  ///
  /// [PatientProfile.fromBirthDate] is the one to reach for when a birth date
  /// has just been collected: this constructor is the unchecked one, so an age
  /// past the coverage can only be built on purpose, and the repository is the
  /// layer that reports an age it holds no standard for.
  PatientProfile({
    required this.sex,
    required this.birthDate,
    required this.measurementDate,
  }) : _age = Age.fromDates(
         birthDate: birthDate,
         measurementDate: measurementDate,
       );

  /// Builds the profile of a child whose birth date is known.
  ///
  /// The age is derived, never entered: a hand-typed age such as "8 months"
  /// hides up to a month of uncertainty, and the WHO tables move by month, so a
  /// rounded input would silently score the child against the wrong reference.
  ///
  /// Throws [ArgumentError] when [measurementDate] is before [birthDate], or
  /// when the resulting age falls outside the published coverage.
  factory PatientProfile.fromBirthDate({
    required Sex sex,
    required DateTime birthDate,
    required DateTime measurementDate,
  }) {
    final profile = PatientProfile(
      sex: sex,
      birthDate: birthDate,
      measurementDate: measurementDate,
    );

    if (profile.age.days > maxDays) {
      throw ArgumentError.value(
        birthDate,
        'birthDate',
        'Age of ${profile.age.days} days (${profile.months.toStringAsFixed(1)} '
            'months) is outside the WHO coverage of $maxDays days.',
      );
    }

    return profile;
  }

  /// Oldest age the bundled standards cover, in months (used by date pickers
  /// and the `0–60 meses` coverage label).
  static const double maxMonths = 60;

  /// Oldest age the bundled WHO Expanded daily tables cover, in days.
  static const int maxDays = 1856;

  final Sex sex;

  /// When the child was born, as the roster record or the date picker states it.
  final DateTime birthDate;

  /// When the standards were read: the instant the age above was derived at, so
  /// a result carries the age it was actually scored with.
  final DateTime measurementDate;

  final Age _age;

  /// Exact age of the child at [measurementDate].
  Age get age => _age;

  /// Age on the axis the WHO standards are published for.
  double get months => _age.months;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PatientProfile &&
          other.sex == sex &&
          other.birthDate == birthDate &&
          other.measurementDate == measurementDate;

  @override
  int get hashCode => Object.hash(sex, birthDate, measurementDate);

  @override
  String toString() => 'PatientProfile(sex: $sex, age: $age)';
}
