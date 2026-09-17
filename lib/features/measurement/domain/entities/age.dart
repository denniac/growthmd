final class Age {
  final int _days;

  const Age._(this._days);

  factory Age.fromDays(int days) {
    if (days < 0) {
      throw ArgumentError.value(
        days,
        'days',
        'Age cannot be negative.',
      );
    }

    return Age._(days);
  }

  factory Age.fromDates({
    required DateTime birthDate,
    required DateTime measurementDate,
  }) {
    final days = measurementDate
        .difference(birthDate)
        .inDays;

    if (days < 0) {
      throw ArgumentError(
        'Measurement date cannot be before birth date.',
      );
    }

    return Age._(days);
  }

  /// Exact age in days.
  int get days => _days;

  /// Age expressed as years using 365.25 days/year.
  double get years => _days / 365.25;

  /// Age expressed as months using 30.4375 days/month.
  double get months => _days / 30.4375;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Age && _days == other._days;

  @override
  int get hashCode => _days.hashCode;

  @override
  String toString() => 'Age($_days days)';
}
