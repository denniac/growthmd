final class Age {
  final int _days;

  const Age._(this._days);

  /// Days in the average month WHO publishes its growth tables for.
  static const double daysPerMonth = 30.4375;

  /// Days in the average year used for [years].
  static const double daysPerYear = 365.25;

  factory Age.fromDays(int days) {
    if (days < 0) {
      throw ArgumentError.value(days, 'days', 'Age cannot be negative.');
    }

    return Age._(days);
  }

  /// Builds an age from a number of months, which is the unit WHO publishes
  /// its growth standards in.
  ///
  /// Fractional months are kept: a two-week-old is 0.5 months, and rounding
  /// away the fraction would place the child in the wrong age band.
  factory Age.fromMonths(double months) {
    if (months < 0) {
      throw ArgumentError.value(months, 'months', 'Age cannot be negative.');
    }

    return Age.fromDays((months * daysPerMonth).round());
  }

  factory Age.fromDates({
    required DateTime birthDate,
    required DateTime measurementDate,
  }) {
    // Normalize to pure UTC calendar days so local time-of-day, UTC/local
    // mismatches or DST transitions never shift the day count by ±1.
    final birthDay = DateTime.utc(
      birthDate.year,
      birthDate.month,
      birthDate.day,
    );
    final measurementDay = DateTime.utc(
      measurementDate.year,
      measurementDate.month,
      measurementDate.day,
    );
    final days = measurementDay.difference(birthDay).inDays;

    if (days < 0) {
      throw ArgumentError('Measurement date cannot be before birth date.');
    }

    return Age._(days);
  }

  /// Exact age in days.
  int get days => _days;

  /// Age expressed as years using 365.25 days/year.
  double get years => _days / daysPerYear;

  /// Age expressed as months using 30.4375 days/month.
  double get months => _days / daysPerMonth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Age && _days == other._days;

  @override
  int get hashCode => _days.hashCode;

  @override
  String toString() => 'Age($_days days)';
}
